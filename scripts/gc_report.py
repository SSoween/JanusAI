#!/usr/bin/env python3
"""
Garbage Collector — Rapport (Option A : PRUDENT)

Ce script analyse la base Open WebUI et génère un rapport sur les fichiers
candidats à la suppression ou au nettoyage. Il NE SUPPRIME RIEN.

Catégories :
  - CHAUD   : modifié il y a < 7 jours
  - TIÈDE   : modifié il y a 7 à 30 jours
  - FROID   : modifié il y a 30 à 90 jours
  - GLACÉ   : modifié il y a > 90 jours → candidat à suppression
  - DOUBLON : même nom + même hash qu'un autre fichier
  - PROTÉGÉ : référencé dans une knowledge base (knowledge_file)

Usage :
    python3 ~/ai-server/scripts/gc_report.py
"""

import os
import sqlite3
import datetime
from pathlib import Path
from collections import defaultdict

# Chemins
WEBUI_DATA = Path("/mnt/ai_data/open-webui")
WEBUI_DB = WEBUI_DATA / "webui.db"
LOG_DIR = Path.home() / "ai-server" / "logs"
REPORT_FILE = LOG_DIR / "gc_report.log"

# Durées (en jours)
HOT_DAYS = 7
WARM_DAYS = 30
COLD_DAYS = 90


def now_str():
    return datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")


def age_days(ts):
    if ts is None:
        return None
    return (datetime.datetime.now() - datetime.datetime.fromtimestamp(ts)).days


def main():
    lines = []
    def out(s=""):
        print(s)
        lines.append(s)

    out("=" * 70)
    out(f"Garbage Collector — Rapport du {now_str()}")
    out("=" * 70)
    out()

    if not WEBUI_DB.exists():
        out(f"❌ Base introuvable : {WEBUI_DB}")
        return

    # Copie pour éviter un lock sur la base en cours d'utilisation
    tmp_db = Path("/tmp/webui_gc_copy.db")
    try:
        src = sqlite3.connect(str(WEBUI_DB))
        src.execute(f"VACUUM INTO '{tmp_db}'")
        src.close()
    except Exception as e:
        out(f"⚠️  Impossible de copier la base : {e}")
        out("   → Réessayer quand Open WebUI est arrêté, ou utiliser la base directement.")
        return

    conn = sqlite3.connect(str(tmp_db))
    cur = conn.cursor()

    # Récupérer tous les fichiers
    cur.execute("""
        SELECT id, filename, created_at, updated_at, hash
        FROM file
        ORDER BY updated_at DESC
    """)
    files = cur.fetchall()

    # Récupérer les file_id protégés (dans une knowledge base)
    cur.execute("SELECT DISTINCT file_id FROM knowledge_file")
    protected_ids = {row[0] for row in cur.fetchall()}
    conn.close()

    out(f"Fichiers indexés  : {len(files)}")
    out(f"Fichiers protégés : {len(protected_ids)}")
    out()

    # Classification
    hot, warm, cold, frozen = [], [], [], []
    by_name_hash = defaultdict(list)  # (filename, hash) -> [ids]
    by_name = defaultdict(list)       # filename -> [ids]

    for fid, fname, c_at, u_at, fhash in files:
        a = age_days(u_at) or 0
        entry = (fid, fname, a, u_at)
        if a < HOT_DAYS:
            hot.append(entry)
        elif a < WARM_DAYS:
            warm.append(entry)
        elif a < COLD_DAYS:
            cold.append(entry)
        else:
            frozen.append(entry)
        by_name_hash[(fname, fhash)].append(fid)
        by_name[fname].append(fid)

    out(f"🔥 CHAUD   (< {HOT_DAYS}j)     : {len(hot)}")
    out(f"🌤️  TIÈDE   ({HOT_DAYS}-{WARM_DAYS}j)   : {len(warm)}")
    out(f"❄️  FROID   ({WARM_DAYS}-{COLD_DAYS}j)   : {len(cold)}")
    out(f"🧊 GLACÉ   (> {COLD_DAYS}j)    : {len(frozen)}")
    out()

    # Doublons
    out("-" * 70)
    out("DOUBLONS DÉTECTÉS (même nom + même hash)")
    out("-" * 70)
    exact_dupes = {k: v for k, v in by_name_hash.items() if len(v) > 1}
    if not exact_dupes:
        out("  Aucun doublon exact.")
    else:
        for (fname, fhash), ids in exact_dupes.items():
            out(f"  • {fname}  ({len(ids)} copies)")
            for fid in ids:
                out(f"      - {fid}")
    out()

    # Candidats à suppression (GLACÉ et non protégé)
    out("-" * 70)
    out(f"CANDIDATS À SUPPRESSION (GLACÉ > {COLD_DAYS}j, non protégés)")
    out("-" * 70)
    candidates = [e for e in frozen if e[0] not in protected_ids]
    if not candidates:
        out("  Aucun fichier candidat aujourd'hui.")
    else:
        for fid, fname, a, u_at in candidates:
            date = datetime.datetime.fromtimestamp(u_at).strftime("%Y-%m-%d")
            out(f"  • {fname}  (dernier accès : {date}, il y a {a}j)")
            out(f"      id = {fid}")
    out()

    # Résumé final
    total_size = 0
    try:
        uploads = WEBUI_DATA / "uploads"
        if uploads.exists():
            for f in uploads.iterdir():
                if f.is_file():
                    total_size += f.stat().st_size
    except Exception:
        pass

    out("-" * 70)
    out(f"Espace utilisé par /uploads : {total_size / 1024 / 1024:.2f} Mo")
    out(f"Espace total /mnt/ai_data   : voir `df -h /mnt/ai_data`")
    out("-" * 70)

    # Écrire le rapport
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    with open(REPORT_FILE, "a") as f:
        f.write("\n".join(lines) + "\n\n")

    print(f"\n✔ Rapport enregistré dans : {REPORT_FILE}")

    # Nettoyer la copie temporaire
    try:
        tmp_db.unlink()
    except Exception:
        pass


if __name__ == "__main__":
    main()
