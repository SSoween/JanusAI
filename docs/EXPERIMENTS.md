### Expérience Colibri (Novembre 2026)

Testé sur Qwen3.8-Flash-Next (125B MoE) avec 2× GTX 1070 + 128 Go RAM.

**Résultat** : Fonctionnel mais lent (~5-8 tok/s) comparé à Strata (23,4 tok/s).
Colibri est optimisé pour faire tourner des modèles géants (700B+) sur du matériel
très limité en streamant depuis le SSD. Sur notre configuration (128 Go RAM),
le modèle tient largement en RAM, donc Colibri passe son temps à faire des
allers-retours CPU/GPU inutiles.

**Verdict** : Strata est le moteur de choix pour Qwen3.8-Flash-Next.
Colibri reste une piste intéressante pour des modèles > 300B sur CF-20/laptop.
