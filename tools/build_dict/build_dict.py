#!/usr/bin/env python3
"""
Pipeline reproductible de generation du dictionnaire francais (Section 9).
Source : Wiktionnaire francais (export wiktextract kaikki.org, licence CC BY-SA).

Usage :
  python tools/build_dict/build_dict.py --input tmp/kaikki-frwiktionary.jsonl.gz
"""

from __future__ import annotations

import argparse
import gzip
import json
import os
import sys
import unicodedata
from collections import Counter
from pathlib import Path

ALLOWED_POS = {
    "noun",
    "verb",
    "adj",
    "adv",
    "prep",
    "pron",
    "conj",
    "det",
    "intj",
    "num",
    "article",
    "participle",
}

FORBIDDEN_TAGS = {
    "proper-noun",
    "abbreviation",
    "initialism",
    "acronym",
    "symbol",
    "letter",
}

SKIP_FORM_TAGS = {
    "table-tags",
    "inflection-template",
    "class",
    "romanization",
}

RARE_OR_NONSTANDARD_TAGS = {
    "archaic",
    "obsolete",
    "dated",
    "rare",
    "slang",
    "vulgar",
    "dialectal",
    "regional",
    "pejorative",
    "literary",
    "form-of",
}


def normalize_word(raw: str) -> str | None:
    """Normalise en majuscules A-Z (accents retires, oe->OE, ae->AE).
    Retourne None si le mot contient espace, tiret, apostrophe ou caractere non-lettre.
    """
    s = raw.strip()
    if not s:
        return None
    s = s.replace("œ", "oe").replace("Œ", "OE").replace("æ", "ae").replace("Æ", "AE")
    decomposed = unicodedata.normalize("NFD", s)
    out: list[str] = []
    for ch in decomposed:
        if unicodedata.category(ch) == "Mn":
            continue
        up = ch.upper()
        if "A" <= up <= "Z":
            out.append(up)
        else:
            return None
    result = "".join(out)
    return result if result else None


def load_word_list(path: Path) -> set[str]:
    words: set[str] = set()
    if not path.exists():
        return words
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        norm = normalize_word(line)
        if norm and 1 <= len(norm) <= 9:
            words.add(norm)
    return words


def has_forbidden_sense_tags(entry: dict) -> bool:
    senses = entry.get("senses") or []
    if not senses:
        return False
    all_forbidden = True
    for sense in senses:
        tags = set(sense.get("tags") or [])
        if not (tags & FORBIDDEN_TAGS):
            all_forbidden = False
            break
    return all_forbidden


def _is_trivial_gloss(gloss: str, raw_word: str) -> bool:
    """Vrai si la glose est juste le mot lui-meme (ex: "goitre" pour goitre)."""
    g = gloss.strip().strip(".")
    if not g or " " in g:
        return False
    ng = normalize_word(g)
    nw = normalize_word(raw_word)
    return ng is not None and nw is not None and ng == nw


def _tag_phrase(tags: set) -> str:
    parts: list[str] = []
    if "participle" in tags:
        parts.append("Participe passé")
    if "feminine" in tags:
        parts.append("féminin")
    elif "masculine" in tags:
        parts.append("masculin")
    if "comparative" in tags:
        parts.append("comparatif")
    if "superlative" in tags:
        parts.append("superlatif")
    if "plural" in tags:
        parts.append("pluriel")
    elif "singular" in tags:
        parts.append("singulier")
    return " ".join(parts)


def _form_of_definition(sense: dict) -> str | None:
    """Synthese FR d'une definition de forme depuis les tags et le mot source."""
    targets = sense.get("form_of") or sense.get("alt_of") or []
    target = ""
    if targets and isinstance(targets[0], dict):
        target = targets[0].get("word", "")
    if not target:
        return None
    phrase = _tag_phrase(set(sense.get("tags") or []))
    if not phrase:
        phrase = "Forme"
    return f"{phrase} de {target}."


def form_tags_definition(tags: set, lemma: str) -> str | None:
    """Definition FR generee pour une forme flechie d'un lemme."""
    phrase = _tag_phrase(tags)
    if not phrase or not lemma:
        return None
    return f"{phrase} de {lemma}."


def extract_definitions(entry: dict, raw_word: str = "") -> list[str]:
    """Extrait les définitions (glosses) depuis les sens de l'entrée.

    Les sens "form-of" sont inclus : dans l'edition francaise du
    Wiktionnaire, leur glose est deja une definition complete
    (ex: "Participe passé féminin singulier du verbe itérer.").
    Les gloses triviales (mot repete) sont ignorees.
    """
    senses = entry.get("senses") or []
    definitions: list[str] = []
    rare_sans_forme = RARE_OR_NONSTANDARD_TAGS - {"form-of"}
    for sense in senses:
        tags = set(sense.get("tags") or [])
        if tags & (FORBIDDEN_TAGS | rare_sans_forme):
            continue
        glosses = sense.get("glosses") or sense.get("definitions") or []
        if isinstance(glosses, str):
            glosses = [glosses]
        kept = []
        for gloss in glosses:
            if gloss and isinstance(gloss, str):
                g = gloss.strip()
                if g and not _is_trivial_gloss(g, raw_word):
                    kept.append(g)
        if not kept and (sense.get("form_of") or sense.get("alt_of")):
            synth = _form_of_definition(sense)
            if synth:
                kept.append(synth)
        definitions.extend(kept)
        if len(definitions) >= 3:
            break
    return definitions[:3]


def fallback_definition(entry: dict, norm: str) -> str:
    """Définition de secours pour les mots sans gloss fourni par la source."""
    pos = entry.get("pos", "")
    return f"Forme de {pos.replace('_', ' ')}" if pos else f"Mot normalisé {norm}"


def tiebreak_commonness_score(entry: dict, norm: str) -> int:
    if not (6 <= len(norm) <= 9):
        return 0
    if entry.get("pos") not in {"noun", "verb", "adj"}:
        return 0
    senses = entry.get("senses") or []
    if not senses:
        return 0
    valid_senses = 0
    derived_count = len(entry.get("derived") or [])
    examples_count = 0
    for sense in senses:
        tags = set(sense.get("tags") or [])
        if tags & (FORBIDDEN_TAGS | RARE_OR_NONSTANDARD_TAGS):
            continue
        if sense.get("form_of") or sense.get("alt_of"):
            continue
        valid_senses += 1
        derived_count += len(sense.get("derived") or [])
        examples_count += len(sense.get("examples") or [])
    if valid_senses == 0:
        return 0
    has_sounds = 1 if entry.get("sounds") else 0
    if valid_senses < 2 and derived_count < 2 and examples_count < 1:
        return 0
    return valid_senses * 3 + derived_count + examples_count * 2 + has_sounds * 2


def build_dictionary(
    input_path: Path,
    output_dict: Path,
    output_tiebreak: Path,
    output_display_words: Path,
    output_definitions: Path,
    inclusions_path: Path,
    exclusions_path: Path,
) -> None:
    # normalized -> (score, display_word) : garde la forme d'affichage la plus "propre" (premiere en ordre alpha)
    words: dict[str, tuple[int, str]] = {}
    tiebreak_scores: dict[str, int] = {}
    definitions: dict[str, list[str]] = {}
    def_priority: dict[str, int] = {}

    def set_definition(norm: str, defs: list[str], priority: int) -> None:
        # Priorite : entree propre (3) > forme generee (1) > fallback (0).
        if defs and priority > def_priority.get(norm, -1):
            definitions[norm] = defs
            def_priority[norm] = priority

    opener = gzip.open if input_path.suffix == ".gz" else open
    print(f"Lecture de {input_path}...", flush=True)
    line_count = 0
    with opener(input_path, "rt", encoding="utf-8") as fh:
        for line in fh:
            line_count += 1
            if line_count % 200000 == 0:
                print(f"  {line_count} entrees traitees, {len(words)} mots...", flush=True)
            entry = json.loads(line)
            if entry.get("lang_code") != "fr":
                continue
            pos = entry.get("pos")
            if pos not in ALLOWED_POS:
                continue
            if has_forbidden_sense_tags(entry):
                continue

            raw_word = entry.get("word", "")
            # Exclure les entrees commencant par une majuscule (noms propres, prenoms, sigles).
            if not raw_word or raw_word[0].isupper():
                continue
            norm = normalize_word(raw_word)
            defs = extract_definitions(entry, raw_word)
            if norm and 2 <= len(norm) <= 9:
                # Garde la forme d'affichage la plus courte / premiere en ordre alpha
                current = words.get(norm)
                if current is None or raw_word < current[1]:
                    words[norm] = (0, raw_word)
                tb_score = tiebreak_commonness_score(entry, norm)
                if tb_score > tiebreak_scores.get(norm, 0):
                    tiebreak_scores[norm] = tb_score
                set_definition(
                    norm, defs or [fallback_definition(entry, norm)], 3 if defs else 0
                )

            # Formes flechies (pluriels, feminins, conjugaisons)
            for form_obj in entry.get("forms") or []:
                ftags = set(form_obj.get("tags") or [])
                if ftags & (SKIP_FORM_TAGS | FORBIDDEN_TAGS):
                    continue
                form_raw = form_obj.get("form", "")
                fnorm = normalize_word(form_raw)
                if fnorm and 2 <= len(fnorm) <= 9:
                    current = words.get(fnorm)
                    if current is None or form_raw < current[1]:
                        words[fnorm] = (0, form_raw)
                    form_def = form_tags_definition(ftags, raw_word)
                    if form_def:
                        set_definition(fnorm, [form_def], 1)
                    elif defs:
                        set_definition(fnorm, defs, 1)
                    else:
                        set_definition(fnorm, [fallback_definition(entry, fnorm)], 0)

    inclusions = load_word_list(inclusions_path)
    exclusions = load_word_list(exclusions_path)
    for w in inclusions:
        norm = normalize_word(w)
        if norm and 1 <= len(norm) <= 9:
            words[norm] = (0, w)
            set_definition(norm, [fallback_definition({}, norm)], 0)
    for w in exclusions:
        norm = normalize_word(w)
        if norm:
            words.pop(norm, None)
            definitions.pop(norm, None)

    sorted_norm_words = sorted(words.keys())

    # Signature anagramme sur tout le dictionnaire pour garantir zero ambiguite en departage.
    sig_counts = Counter("".join(sorted(w)) for w in sorted_norm_words if 6 <= len(w) <= 9)
    unambiguous_common = [
        w
        for w, score in sorted(
            tiebreak_scores.items(), key=lambda kv: (-kv[1], kv[0])
        )
        if w in words and sig_counts["".join(sorted(w))] == 1
    ]
    # Limiter a ~2000 mots courants les plus traduits (minimum 500 requis).
    tiebreak_words = sorted(unambiguous_common[:2000])

    output_dict.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(output_dict, "wt", encoding="utf-8", compresslevel=9) as out:
        out.write("\n".join(sorted_norm_words))
        out.write("\n")

    output_tiebreak.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(output_tiebreak, "wt", encoding="utf-8", compresslevel=9) as out:
        out.write("\n".join(tiebreak_words))
        out.write("\n")

    # Fichier display words : normalized \t display (forme accentuee)
    output_display_words.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(output_display_words, "wt", encoding="utf-8", compresslevel=9) as out:
        for norm in sorted_norm_words:
            display = words[norm][1]
            out.write(f"{norm}\t{display}\n")

    # Fichier definitions : normalized \t definition1 | definition2 | ...
    output_definitions.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(output_definitions, "wt", encoding="utf-8", compresslevel=9) as out:
        for norm in sorted_norm_words:
            defs = definitions.get(norm)
            if defs:
                out.write(f"{norm}\t{' | '.join(defs)}\n")

    size_kb = output_dict.stat().st_size / 1024
    tb_kb = output_tiebreak.stat().st_size / 1024
    dw_kb = output_display_words.stat().st_size / 1024
    def_kb = output_definitions.stat().st_size / 1024
    print(f"Termine : {len(sorted_norm_words)} mots -> {output_dict} ({size_kb:.1f} Ko)")
    print(f"Departage : {len(tiebreak_words)} mots -> {output_tiebreak} ({tb_kb:.1f} Ko)")
    print(f"Formes affichees : {len(sorted_norm_words)} mots -> {output_display_words} ({dw_kb:.1f} Ko)")
    print(f"Definitions : {len([d for d in definitions if d in words])} mots -> {output_definitions} ({def_kb:.1f} Ko)")


def main() -> int:
    root = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--input",
        type=Path,
        default=root / "tmp" / "kaikki-frwiktionary.jsonl.gz",
    )
    parser.add_argument(
        "--out-dict",
        type=Path,
        default=root / "packages" / "gilous_dict" / "lib" / "assets" / "fr_words_1_9.txt.gz",
    )
    parser.add_argument(
        "--out-tiebreak",
        type=Path,
        default=root / "packages" / "gilous_dict" / "lib" / "assets" / "fr_tiebreak.txt.gz",
    )
    parser.add_argument(
        "--out-display-words",
        type=Path,
        default=root / "packages" / "gilous_dict" / "lib" / "assets" / "fr_display_words.txt.gz",
    )
    parser.add_argument(
        "--out-definitions",
        type=Path,
        default=root / "packages" / "gilous_dict" / "lib" / "assets" / "fr_definitions.txt.gz",
    )
    args = parser.parse_args()
    if not args.input.exists():
        print(f"Fichier source introuvable : {args.input}", file=sys.stderr)
        return 1

    build_dictionary(
        input_path=args.input,
        output_dict=args.out_dict,
        output_tiebreak=args.out_tiebreak,
        output_display_words=args.out_display_words,
        output_definitions=args.out_definitions,
        inclusions_path=Path(__file__).resolve().parent / "inclusions.txt",
        exclusions_path=Path(__file__).resolve().parent / "exclusions.txt",
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
