#!/usr/bin/env bash
# Test fonctionnel de bout en bout : passage d'une commande via le formulaire HTML,
# puis vérification de la décrémentation du stock en base.
set -euo pipefail
BASE="${BASE:-http://localhost:8080/UniShop}"
ID="${1:-2}"
avant=$(curl -s "$BASE/produit?id=$ID" | grep -o 'Stock disponible : [0-9]*' | grep -o '[0-9]*$')
echo "Stock avant : $avant"
curl -s -X POST "$BASE/commande" \
  --data-urlencode "produitId=$ID" --data-urlencode "quantite=1" \
  --data-urlencode "nom=Étudiant Test" --data-urlencode "email=etudiant@insat.tn" \
  | grep -o 'Numéro de commande : <strong>#[0-9]*' || { echo "Échec de la commande"; exit 1; }
apres=$(curl -s "$BASE/produit?id=$ID" | grep -o 'Stock disponible : [0-9]*' | grep -o '[0-9]*$')
echo "Stock après : $apres"
[ "$apres" -eq $((avant - 1)) ] && echo "OK : stock décrémenté" || { echo "KO"; exit 1; }
# Cas d'erreur : quantité supérieure au stock -> message métier, pas d'erreur 500
curl -s -X POST "$BASE/commande" --data "produitId=$ID&quantite=100000&nom=Test&email=t@t.tn" \
  | grep -o 'Stock insuffisant[^<]*' && echo "OK : stock insuffisant géré"
