# Pipeline de génération du dictionnaire (`tools/build_dict`)

- **Source** : Wiktionnaire français via export `wiktextract` (`kaikki.org-dictionary-French.jsonl.gz`), licence **CC BY-SA**.
- **Règles appliquées** (section 9) :
  - Entrées `lang_code == "fr"`, natures grammaticales valides (noms communs, verbes, adjectifs, adverbes, prépositions, etc.) et formes fléchies associées.
  - Exclusion des noms propres, prénoms, sigles, abréviations, symboles, entrées à majuscule initiale, locutions avec espace/tiret/apostrophe.
  - Normalisation A–Z sans accent, ligatures `œ → OE` et `æ → AE`.
  - Longueur filtrée de 1 à 9 lettres (`inclusions.txt` et `exclusions.txt` appliqués).
  - Départage : jusqu'à 2 000 mots courants de 6 à 9 lettres sans aucune ambiguïté d'anagramme dans tout le dictionnaire.

## Régénération

```bash
curl -L -o tmp/kaikki-french.jsonl.gz https://kaikki.org/dictionary/French/kaikki.org-dictionary-French.jsonl.gz
python tools/build_dict/build_dict.py --input tmp/kaikki-french.jsonl.gz
```
